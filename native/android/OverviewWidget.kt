package com.serverbox.serverbox

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.util.Base64
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray

class OverviewWidget: AppWidgetProvider() {
    private fun prefs(c:Context) = c.getSharedPreferences("rack_cards", Context.MODE_PRIVATE)
    override fun onUpdate(c: Context, manager: AppWidgetManager, ids: IntArray) {
        val data=prefs(c)
        val cards=JSONArray(data.getString("cards","[]") ?: "[]")
        for(id in ids){
            val view = RemoteViews(c.packageName, R.layout.rack_overview)
            val saved = data.getString("widget$id",null)
            val index=(0 until cards.length()).firstOrNull { cards.getJSONObject(it).getString("id")==saved } ?: 0
            if(cards.length()>0){
                val item=cards.getJSONObject(index)
                val bytes=Base64.decode(item.getString("image"),Base64.DEFAULT)
                view.setImageViewBitmap(R.id.card,BitmapFactory.decodeByteArray(bytes,0,bytes.size))
                view.setContentDescription(R.id.card,item.getString("name"))
                view.setViewVisibility(R.id.empty,View.GONE)
                view.setViewVisibility(R.id.card,View.VISIBLE)
            } else {
                view.setViewVisibility(R.id.card,View.GONE)
                view.setViewVisibility(R.id.empty,View.VISIBLE)
            }
            view.setViewVisibility(R.id.next_card,if(cards.length()>1) View.VISIBLE else View.GONE)
            val next=Intent(c,OverviewWidget::class.java).setAction("rackbox.NEXT").putExtra("id",id)
            view.setOnClickPendingIntent(R.id.next_card,PendingIntent.getBroadcast(c,id,next,PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
            c.packageManager.getLaunchIntentForPackage(c.packageName)?.let {
                view.setOnClickPendingIntent(R.id.summary, PendingIntent.getActivity(c,0,it,PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
            }
            manager.updateAppWidget(id,view)
        }
    }
    override fun onReceive(context:Context, intent:Intent) {
        if(intent.action!="rackbox.NEXT"){super.onReceive(context,intent);return}
        val id=intent.getIntExtra("id",-1)
        val data=prefs(context)
        val cards=JSONArray(data.getString("cards","[]") ?: "[]")
        if(cards.length()<2)return
        val current=data.getString("widget$id",null)
        val i=(0 until cards.length()).firstOrNull{cards.getJSONObject(it).getString("id")==current}?:0
        data.edit().putString("widget$id",cards.getJSONObject((i+1)%cards.length()).getString("id")).apply()
        onUpdate(context,AppWidgetManager.getInstance(context),intArrayOf(id))
    }
    override fun onDeleted(context:Context, ids:IntArray){
        val target=prefs(context).edit()
        for(id in ids)target.remove("widget$id")
        target.apply()
    }
    fun publish(context:Context, json:String?) {
        val target=prefs(context).edit()
        if(json==null)target.clear() else target.putString("cards",json)
        target.apply()
        val manager=AppWidgetManager.getInstance(context)
        onUpdate(context,manager,manager.getAppWidgetIds(ComponentName(context,OverviewWidget::class.java)))
    }
}
